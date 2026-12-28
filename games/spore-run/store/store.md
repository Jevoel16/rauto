# Store page

Everything to paste or upload for Don't Wake the Mushroom. Sizes were checked on 2026-12-28 in Roblox's [icon](https://create.roblox.com/docs/production/publishing/experience-icons) and [thumbnail](https://create.roblox.com/docs/production/publishing/thumbnails) guides.

## Title

```
🍄 Don't Wake the Mushroom!
```

## Description

At most 1,000 characters.

```
🍄 Sneak in. Grab a mushroom. RUN!

A giant mushroom sleeps at the end of every biome. Pick something and it wakes up. Get home before it catches you!

🏃 8 BIOMES: mud, fog, ice, wind, lava and more. Faster boots take you farther.
🌱 GROW mushrooms that earn coins, even while you're away.
🧪 BREW toxic ones into potions to use, give or sell.
🔨 FIGHT a mushroom to take it out of your garden.
🚪 SECRET WORLDS: a hidden portal every hour. One player, 5 minutes and a boss that keeps getting faster.
🐗 RIDES: spin the wheel for brooms and boars.
❓ DAILY QUIZ about real mushrooms at 12:00 UTC. Every right answer is a free spin!
💧 FRIENDS: water gardens, trade potions and dance to the music box.
☔ SPORE RAIN: better mushrooms every 8 minutes.
📖 COLLECT 200 kinds and one secret mushroom.
🏆 39 achievements and 3 leaderboards.

Tip: two warning signs on a mushroom mean toxic!

Just a game: never pick or eat wild mushrooms.
```

## Images

| File                     | Where it goes          | Alt text                                                                  |
| ------------------------ | ---------------------- | ------------------------------------------------------------------------- |
| `icon.png`               | Icon, 512 x 512        | none needed                                                               |
| `thumbnail-1-chase.png`  | Thumbnail, first       | A player runs from a giant angry mushroom while carrying a glowing one    |
| `thumbnail-2-sneak.png`  | Thumbnail              | A player tiptoes past a giant sleeping mushroom                           |
| `thumbnail-3-garden.png` | Thumbnail              | Mushrooms with happy faces earn coins in front of snowy mountains         |
| `thumbnail-4-path.png`   | Thumbnail              | One long path through snow, sand, pink forest and lava, between mountains |
| `thumbnail-5-secret.png` | Thumbnail              | A player runs from a giant mushroom boss at night                         |

The scenes use the game's own models, posed for the picture. The numbers over the mushrooms are what those kinds really earn. Keep 2 to 5 thumbnails active on the **Home Page** tab: Roblox then shows each player the one that works best.

## Pass and products

Create these after the first publish. The prices are suggestions.

| Name         | Type              | Image                      | Price     | Paste the ID in                      |
| ------------ | ----------------- | -------------------------- | --------- | ------------------------------------ |
| Big Basket   | Pass              | `pass-big-basket.png`      | 99 Robux  | `src/shared/Passes.luau`, `bigBasket` |
| Speed Potion | Developer product | `product-speed-potion.png` | 15 Robux  | `src/shared/Products.luau`, `speedPotion` |
| Ride Spin    | Developer product | `product-ride-spin.png`    | 39 Robux  | `src/shared/Products.luau`, `rideRoll` |

- Big Basket: "5 more basket slots, for good."
- Speed Potion: "+6 speed for 5 minutes."
- Ride Spin: "One spin of the ride wheel. The odds are shown in the game." Keep this one **unlisted**, because its result is random.

## Badges

All 39 achievements have one. Names, texts, order and pictures are in [badges.md](badges.md).

## Settings

- Server size: 8. There are 8 gardens.
- Devices: computer, phone and tablet. A controller can pick, fight and fly, but not open every page.
- **Allow Mesh / Image APIs:** on. Without it, players see plain blocks.
- **Enable Studio Access to API Services:** on while testing saves.

## Maturity questionnaire

You answer it, by what is in the game:

- Paid random items: yes, the ride spins.
- Violence: mild and cartoonish. Mushrooms knock players over, and players bonk mushrooms in garden fights.
- Fear: mild. A chase, and one dark section.
- Blood, gambling, alcohol, romance, strong language: none.
- Keep particles on a hit any color but red. Roblox counts red ones as blood.
- Players can't write text to each other except in Roblox's own chat.

## Steps

1. Open `build/spore-run.rbxl` in Studio, then **File > Publish to Roblox** and create a new experience. Keep it private.
2. On the Creator Dashboard, go to **Configurations > Places**, open the start place and set its icon and thumbnails.
3. Paste the title and the description, and fill in the settings above.
4. Answer the maturity questionnaire.
5. Create the pass and the two products, then paste the IDs in the files above. Build and publish again.
6. Play it once on the real servers. Check that coins are still there after rejoining, and buy one of each.
7. Set the game to public.

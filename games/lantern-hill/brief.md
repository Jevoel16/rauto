# Lantern Hill (working title)

- **Pitch:** Turn a paper bench on a quiet hill into the workshop that lights the whole festival.
- **Players do this over and over:** machines make coins, the player collects them, then steps on the next pad to build something bigger.
- **Reason to come back:** progress is saved, and the hill gets brighter with every build.
- **First five minutes:** spawn on your own plot, step on the free first pad, collect coins, and have 5 of the 10 builds standing.
- **For sale:** one game pass, 2x Coins, suggested price 149 Robux. It doubles what the machines make, for good.
- **Leave out for now:** starting over for a bonus, visiting perks, boosts, daily rewards, more passes.

All 10 builds take about 20 minutes without the pass.

## Map

Not built yet. The server stops with a message naming the first missing piece. Everything goes in `Workspace.Map`:

```
Plots/
  Plot1/ to Plot6/
    Spawn       part, where the owner appears
    Collector   part, stepped on to collect coins
    Pads/       one part for each build, named by its id
    Builds/     one model for each build, named by its id
```

The ids are in `src/shared/Builds.luau`. Set the server size to 6 when publishing, one player for each plot.

## Place

- Place ID: not published
- 2x Coins pass ID: not created (goes in `src/shared/Passes.luau`)

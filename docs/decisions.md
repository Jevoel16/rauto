# Decisions

## Studio's own MCP server, no bot of mine

**Problem:** Claude has to build and test inside Roblox Studio.
**Options:** Studio's built-in MCP server, a community server, or clicking through Studio with screenshots.
**Choice:** the built-in one. Roblox maintains it, and it covers scripts, parts, playtests and screenshots.
**Trade-off:** Studio has to be open on this PC, so games can't be built in CI or in the cloud.

## Files are the source, Studio is the workshop

**Problem:** a Studio place is one binary file, so git can't show what changed.
**Options:** keep only the place file, sync live with `rojo serve`, or build the place from files.
**Choice:** build it. Scripts live in `src/`, and `save-map` copies `Workspace.Map` back to `map.rbxm`.
**Trade-off:** the place is reopened after a script change, and anything built outside `Workspace.Map` is lost. Live sync would skip the reopening, but needs a plugin and a click to connect each time.

## Rokit installed straight from its release in CI

**Problem:** CI needs Rokit.
**Options:** the `setup-rokit` action or a download with a checksum.
**Choice:** the download. It avoids trusting a small third-party action.
**Trade-off:** a Rokit update means changing the version and the checksum by hand.

## Toxic or Tasty: normal movement, not Server Authority

**Problem:** a cheater can move faster than their stats allow and reach mushrooms first.
**Options:** Roblox's Server Authority mode, or normal movement with server checks on every action.
**Choice:** normal movement. The server checks distance for picking, selling, brewing and trading, and never sends the poison answer. It also gives each player a distance budget that refills at their top speed (`src/server/Pace.luau`). Someone who teleports, or runs too fast for long, is put back.
**Trade-off:** a cheater can still move 25% too fast, make one short jump of about 6 seconds' running, or fly. A player whose connection stalls for more than about 7 seconds while moving can be put back too. Server Authority would block all of it but needs movement code written its way, so it waits until the game has enough players for cheating to matter.

## Toxic or Tasty: notebook pictures are live 3D views

**Problem:** 200 kinds each need a picture.
**Options:** draw and upload 200 images, or show the real model in a `ViewportFrame`.
**Choice:** the real model, 12 to a page.
**Trade-off:** more work for the player's device than an image, which is why it's paged. Nothing to upload or have moderated, and the picture always matches the mushroom.

## Toxic or Tasty: models built by the server from numbers

**Problem:** the simple parts looked blocky, and custom models normally have to be uploaded.
**Options:** Roblox's model generator, free store models, uploaded meshes, or meshes built while the game runs.
**Choice:** build them on the server with `EditableMesh` and share them as datamodel content. The shapes are plain numbers, so git shows every change and Lune can test them.
**Trade-off:** a published game needs "Allow Mesh / Image APIs" turned on, and the finished look only shows while playing. If building fails, the simple parts stay.

## Toxic or Tasty: quiz questions stay on the server

**Problem:** everything in `src/shared` is copied to players' devices, where a cheater could read the quiz answers.
**Options:** keep the bank in `src/shared` with the other rules, or in `src/server`.
**Choice:** the rules are shared, the bank is on the server. A player gets one question at a time, and its answer only after it closes. The bank has no Roblox services in it, so Lune can still test it.
**Trade-off:** the repo is public, so someone could look the answers up there. The prize is small and paid once a day, so that is acceptable.

## Toxic or Tasty: quiz winners per server

**Problem:** many servers run the quiz at the same moment.
**Options:** one winner across all servers with MemoryStore, or winners on each server.
**Choice:** each server has its own. Players see the people they beat, and nothing can fail between servers.
**Trade-off:** a player alone on a server has nobody to beat, so winning also needs 10 of 20 right.

## Toxic or Tasty: panel textures painted in code

**Problem:** panels and buttons were flat colours that didn't match the wooden camp.
**Options:** upload texture images, or paint them on the player's device with `EditableImage`.
**Choice:** paint them. It works like the models: numbers in git, tests in Lune, nothing to upload.
**Trade-off:** it needs the same "Allow Mesh / Image APIs" setting. The texture lies over button text, so it has to stay faint, and a test checks that.

## Toxic or Tasty: rides that stay a mystery

**Problem:** the rides in a chest should be a surprise, but Roblox wants every outcome and its odds shown before a paid spin.
**Options:** show names and pictures, or show each ride as a silhouette with its rarity and exact chance.
**Choice:** the silhouette. Every ride is listed with its real chance, down to 0.000002%, and nothing is rounded.
**Trade-off:** Roblox's page on paid random items doesn't mention unnamed prizes. Check it again before turning on paid spins. Showing the names is a small change in `Panel.luau`.

## Toxic or Tasty: one server at a time per save

**Problem:** a player who changes servers quickly could load an old save, and either server could then overwrite the newer one.
**Options:** a library such as ProfileStore, or a small lock stored next to the progress.
**Choice:** the lock, in `src/server/SaveLock.luau`. The new server waits up to 35 seconds for the last one to let go, and a save from a server without the lock is refused.
**Trade-off:** after a server crash, a player waits up to 3 minutes before they can join again. Servers still running the version from before the lock ignore it, so restart all servers after publishing this one.

## Toxic or Tasty: planted Caplings can't be stolen

**Problem:** taking things from other players is exciting, but losing a favourite makes young players quit.
**Options:** steal anything, steal nothing, or steal only what is still being carried.
**Choice:** gardens are always safe. A later version may let players bump a giant mushroom out of someone's hands on the way home.
**Trade-off:** less rivalry between gardens, so the excitement has to come from the race to the mushroom.

## Toxic or Tasty: pads react to standing, checked by the server

**Problem:** pads share their coins with the shop, and a player walking past shouldn't spend any.
**Options:** `Touched` events, prompts, or the server looking at where owners stand.
**Choice:** the server looks five times a second and buys after 0.7 seconds of standing. It needs no request from the player's device, so there is nothing to fake.
**Trade-off:** buying feels a moment slower than touching.

## Toxic or Tasty: no more roles

**Problem:** the game became a tycoon, and choosing between Witch and Forager split stats and progress in two.
**Options:** keep roles as a side system, turn their levels into a garden level, or remove them.
**Choice:** remove them. Stats and coins now open far zones, so eating, selling and planting all lead to the same goal.
**Trade-off:** potions no longer last longer with practice. Old saves keep the better of their two sets of stats.

## Toxic or Tasty: hedges on the player's screen

**Problem:** the same zone is open for one player and closed for another.
**Options:** collision groups on the server, one group for each zone, or a hedge that only exists on the screen of players who need it.
**Choice:** the hedge on the screen, with the server checking every second who stands where. It also refuses picks in a closed zone.
**Trade-off:** a cheater can look inside for up to a second before being put back.

## Toxic or Tasty: the server keeps a fight, screens draw it

**Problem:** a mushroom that walks, leans back and stomps has to look smooth and can't be cheated.
**Options:** a physical character moved by the server, a fight on the player's device, or numbers on the server that every screen draws.
**Choice:** the numbers. The server moves a point ten times a second, checks distances and counts health. Each screen moves the model smoothly toward that point.
**Trade-off:** with a slow connection a stomp can hit just outside the ring, so the ring appears 0.8 seconds ahead.

## Don't Wake the Mushroom: a second game, not an update

**Problem:** the straight path changes the map, the goal and most numbers of Toxic or Tasty.
**Options:** replace the forest, or copy the game and change the copy.
**Choice:** a copy in `games/spore-run`. Toxic or Tasty stays as it is, and the two can be compared with real players.
**Trade-off:** a fix in shared parts, such as saving or the quiz, has to be made twice.

## Don't Wake the Mushroom: speed instead of gates

**Problem:** far sections need a reason to wait.
**Options:** gates with a price, or keepers that are too fast for beginners.
**Choice:** keepers. Anyone can walk anywhere and look, but only fast boots bring something home.
**Trade-off:** a lucky beginner can get a rare mushroom early when the keeper chases someone else.

## Don't Wake the Mushroom: a mushroom is yours at the line

**Problem:** leaving, resetting or teleporting home would be ways past the keeper.
**Options:** block each of them, or decide that nothing counts until it is home.
**Choice:** what was picked on this trip is kept apart. It isn't saved, dying drops it, and "Go home" waits.
**Trade-off:** someone who loses their connection on the way back loses that trip.

## Don't Wake the Mushroom: secret worlds are built by code

**Problem:** a land 600 studs across, up to three at once, and nobody should learn the hiding places by heart.
**Options:** big maps made by hand in Studio, or terrain written by a script when a portal opens.
**Choice:** the script. Every world is new, the map file stays small, and the land is gone again after the trip.
**Trade-off:** nothing in these worlds is placed by hand, so they have no special landmarks.

## Don't Wake the Mushroom: debuffs that everyone feels

**Problem:** a fast player with a charm didn't notice the sections. The cold needed 12 seconds, and crossing a section takes 4.
**Options:** a limit on protection, or stronger debuffs with a weaker charm.
**Choice:** stronger debuffs, a charm of at most 40%, and cold within 3 seconds. Keepers feel the same slowdown, so the speed on each sign is still enough.
**Trade-off:** the charm that players already bought protects less than before.

## Don't Wake the Mushroom: keepers that stay close

**Problem:** keepers were left behind by anyone a little faster, so the chase was over after a few seconds.
**Options:** double every keeper's speed, or let them sprint only while they are far behind.
**Choice:** the sprint. Doubling everything would make most sections impossible, because the best boots and ride reach 79.
**Trade-off:** a keeper is always near, also for players who are much too fast for it.

## Don't Wake the Mushroom: land written by code

**Problem:** the map looked like it floated, with brown walls around it.
**Options:** terrain painted by hand in Studio, or written by a script when the server starts.
**Choice:** the script. The map file stays small, and each section can have its own ground, plants and mountains.
**Trade-off:** the land appears a few seconds after a new server starts.

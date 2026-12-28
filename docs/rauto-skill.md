---
name: rauto
description: Build a Roblox game from a prompt, inside Roblox Studio. Use when the user describes a Roblox game to make, or asks to change, fix, playtest or prepare for publishing a game in rauto. Works in C:\Users\Admin\Desktop\roblox-auto with the Roblox Studio MCP tools, and keeps each game's scripts and map in git. Not for playing Roblox, buying or selling Robux, or games in other engines.
---

# Rauto: build a Roblox game from a prompt

Work in `C:\Users\Admin\Desktop\roblox-auto`. Read its `CLAUDE.md` first. The user describes a game. You plan it, write it, build the map, playtest it and fix what you find.

## Before starting

Call `list_roblox_studios`. If the tool is missing or lists nothing, point the user to `docs/setup.md` and say which step is left. You can still write the brief, scripts and tests, but say that nothing has been playtested.

If a tool behaves differently from this file, trust the tool's own description, then fix this file.

## 1. Brief

1. Pick a short lowercase-hyphen name. Copy `template/` to `games/<name>/` and set `name` in its `default.project.json`.
2. Fill in `brief.md`. Decide the small things yourself. Ask only when two readings of the prompt would give two different games.
3. Keep the first version to one main loop that can be finished and played. Put other ideas under "Leave out for now".
4. Show the user the brief in a few lines, then carry on building.

The theme, names and characters must be original. Don't copy another game's map, art or name, and don't use brands or characters from films, anime or other games.

## 2. Scripts

- `src/shared` holds the rules and numbers: plain functions with no Roblox services, so Lune can test them. `src/server` holds everything that decides something. `src/client` holds input, UI and effects. Create it when it is needed.
- **The server decides.** Never trust a price, amount, position or item sent by a client. Check the type and range of every RemoteEvent argument, and limit how often each player can fire it.
- Rounds, purchases and anything else that moves through steps get one status and one transition function, listed in `docs/state-machines.md`.
- Save progress with `UpdateAsync` in `pcall`. Save when a player leaves and in `BindToClose`. If loading fails, don't save over the old data with empty data.
- Products use one `ProcessReceipt`. Grant and save first, then return `PurchaseGranted`. The same receipt must never grant twice.
- Each new function with logic gets a test in `games/<name>/tests/`.

Check with `stylua .`, `selene lune tests template games` and `lune run test`.

## 3. Map

1. `lune run build <name>` writes `build/<name>.rbxl`.
2. Open it with `open_place`, using its absolute path.
3. Build inside `Workspace.Map` only. Everything outside that folder is lost at the next build, terrain included. Use `execute_luau` for parts and `generate_procedural_model` or `generate_mesh` for props. Anchor what shouldn't fall.
4. Lighting and other service settings go in `default.project.json`, not in Studio.
5. Look at it with `screen_capture` from the player's height and from above.
6. `save_place`, then `lune run save-map <name>`. **Always do both before the next build.** If you forgot, the last place is in `build/<name>.old.rbxl`.

Scripts are edited in `src/`, never in Studio: a build replaces what Studio has.

Lessons from building:

- Studio gets a new `studio_id` each time a place closes. Call `list_roblox_studios` again, a few seconds later.
- `close_place` waits on a save prompt. Call `save_place` first, close, and only then build, or Studio's save replaces the new build.
- `character_navigation` can time out on long walks. For tests, move the character with `PivotTo` on the server. Toxic or Tasty puts teleporting players back, so first run `workspace:SetAttribute("AllowTeleport", true)` on the server. It only works in Studio.
- A `ScreenGui` made in a script needs `ZIndexBehavior = Sibling`, or a panel hides its own contents.
- After turning the phone view off, the world can show black until the next playtest. That is Studio, not the game.
- The phone view ignores the E key. Test prompts in the normal view.
- To test long timers, shorten them in the source for one build, then put them back before committing.
- If Studio is in Play mode and you didn't start it, the user may be playing. Check before stopping it.
- Creator Store audio from random users may be stolen. Use Roblox's own sounds or Pro Sound Effects, and tell the user you can't hear them.
- `user_mouse_input` uses the game's own coordinates, not the screenshot's, which can be scaled. Click with `instance_path`, or read `AbsolutePosition` first.
- The phone view resets when a place closes. Set it again before each phone check.
- For better models without uploads, copy `Shapes.luau`, `Designs.luau` and `MeshMaker.luau` from `games/toxic-or-tasty`. Triangles go counterclockwise, and each mesh must be centred.
- Terrain is drawn 2 studs above the top of a filled block. Water needs `WriteVoxelChannels`. Grass and water settings go in `default.project.json`, because scripts can't set `Decoration`.
- Anything secret, such as quiz answers, goes in `src/server`. Players' devices can read all of `src/shared`.
- For textured panels without uploads, copy `Paint.luau` and `Ui.skin` from `games/toxic-or-tasty`. A texture inside a `Folder` is skipped by list layouts but not by `UIPadding`, and it draws over a button's own text.
- Wrap decoration in `pcall`, so it can never stop the game from starting.
- Say plainly which items on a list of ideas were built and which weren't.
- Check free memory before a test with several players. Each one opens another window.

- Roblox lifts a jumping character over ledges higher than its `JumpHeight`: 1 to 3.5 studs, depending on the part's thickness and which side of a cylinder it meets. Measure each jump in a playtest with a scripted character before calling a course possible or impossible.
- A model with `ModelStreamingMode = Persistent` reaches every player's device from any distance. Never use it for something secret.
- Looping over a table with number keys that don't start at 1 has no fixed order. Number parts from a sorted list.
- Studio's own shortcuts work during a playtest. Ctrl+A then Ctrl+D, easy to press while steering with Ctrl held, copies the whole world on that player's screen: mushrooms nobody can pick, a second map. When something exists on the client but not on the server, look for a second folder with the same name.
- A `TextBox` can't get focus while Studio's window is in the background. Set its `Text` to test a search.
- `Model:GetBoundingBox` gives its size along the first part's axes. Use the longest of all three to frame a picture.
- A `BillboardGui` inside a `ScreenGui` isn't drawn, and one with `AlwaysOnTop` doesn't show in captures. Put it straight in `PlayerGui` with an `Adornee`.
- `StudsOffsetWorldSpace` follows the axes of the part, and a cylinder disc lies on its side. Hang the billboard on an `Attachment` turned upright.
- Moving a scripted character off and on a pad needs about a second each way, or the server misses the step.
- A model without a `PrimaryPart` can take the tilt of one of its parts. Set `WorldPivot` before moving it with `PivotTo`.
- Run `stylua .` from the repo root. From a game's folder it misses `stylua.toml` and reformats everything.
- `screen_capture` with a camera position leaves the playtest's camera fixed there. Set `CameraType` back to `Custom` before testing prompts.
- A capture right after a camera jump can show half a cave dark. The light is still catching up: wait 8 seconds and capture again before calling it a bug.
- To press a prompt from a script, `InputHoldBegin` only works on the one that is showing, which is the nearest one. Read its `ActionText` first.
- Setting a character's `CFrame` every frame stops its walking. To push a player who runs, give the floor an `AssemblyLinearVelocity`.
- With streaming on, parts of the map arrive on a player's device after its scripts start. Listen to `ChildAdded` as well as looping over `GetChildren`.
- To test a chase, make the character really run with `Humanoid:MoveTo`, in steps shorter than 8 seconds. `Player:Move` is undone by the control script.
- Taking a photo material off a mesh makes it much brighter. Darken its colour in the same change.

A free model from the Creator Store can carry hidden scripts. Read every script in it before keeping it, and delete any that you don't need.

## 4. Playtest

After each build: `close_place`, `lune run build <name>`, `open_place`, `start_stop_play`. Then play it as a new player would, with `character_navigation`, `user_keyboard_input` and `user_mouse_input`:

- the first five minutes from the brief, start to end
- the main loop, twice
- every button, shop item and way to die or lose
- a phone-sized screen, since many players are on phones

Read `get_console_output` after each run. Fix every error and test again. Stop play before editing.

Data saving needs a published place with "Enable Studio Access to API Services" on. If that isn't set up, say that saving wasn't tested.

## 5. Finish

- Commit the game by path: `games/<name>`.
- Tell the user what the game is, what you playtested, what you couldn't test and what to try themselves.
- Offer to open the place in Studio so they can play it.

## Publishing and money

- **Never publish, change a game's visibility, set a price or create a pass or product yourself.** Give the user the steps from `docs/publishing.md`.
- Tell the user which passes and products to create. They paste the IDs back to you.
- Prices are in Robux and always shown before buying. No fake timers, and no pressure aimed at children. Random paid items are banned in some countries, so only add them when the user asks. Then show every outcome's odds above the buy button, check `ArePaidRandomItemsRestricted` on the server, never let a roll be worth nothing, and offer a free way to get one.
- Robux become money only through Roblox's Developer Exchange. Never help sell them to other people.
- The content and maturity questionnaire is the user's to answer. Suggest answers from what is in the game.

When the user says something didn't work, fix the game, then add what was learned to this file.

<a id="top"></a>

<h1 align="center">Rauto</h1>
<p align="center">Builds Roblox games from a prompt, with Claude working inside Roblox Studio.</p>

<p align="center">
  <a href="https://github.com/Jevoel16/rauto/actions/workflows/ci.yml"><img src="https://img.shields.io/github/actions/workflow/status/Jevoel16/rauto/ci.yml?branch=main&label=CI&style=flat" alt="CI"></a>
  <img src="https://img.shields.io/badge/version-0.0.0-blue?style=flat" alt="Version 0.0.0">
  <img src="https://img.shields.io/badge/platform-Roblox%20Studio-lightgrey?style=flat" alt="Platform: Roblox Studio">
  <img src="https://img.shields.io/badge/Rojo-7.8-green?style=flat" alt="Rojo 7.8">
</p>

<p align="center">
  <a href="#about">About</a> · <a href="#features">Features</a> · <a href="#tech-stack">Tech Stack</a> · <a href="#architecture">Architecture</a> · <a href="#getting-started">Getting Started</a> · <a href="#usage">Usage</a>
</p>

---

## About

I describe a game and Claude builds it in Roblox Studio: scripts, map and playtest. I built this to try small game ideas quickly while keeping the code readable and in git. I still publish each game by hand. Design choices are in [docs/decisions.md](docs/decisions.md).

## Features

- Starts every game from a one-page brief: the main loop, the first five minutes and what's for sale.
- Keeps scripts as text files, so every change shows up in git.
- Tests game rules without opening Studio.
- Copies the map built in Studio back into the project with one command.
- Keeps the previous place file on each build, in case the map wasn't saved.

## Tech Stack

Luau · Rojo 7.8.1 · Lune 0.11.2 · StyLua 2.7.0 · Selene 0.33.0 · Rokit 1.2.0 · Roblox Studio MCP server

## Architecture

```mermaid
flowchart LR
  Me[My prompt] --> Claude[Claude: rauto skill]
  Claude --> Files[games/name: brief, scripts, map]
  Files -->|lune run build| Place[build/name.rbxl]
  Place --> Studio[Roblox Studio]
  Claude <-->|MCP: build, playtest, screenshots| Studio
  Studio -->|lune run save-map| Files
  Studio -->|I publish by hand| Roblox
```

What the project does about cheaters and Studio access is in [docs/security.md](docs/security.md).

## Getting Started

Needs Windows, [Rokit](https://github.com/rojo-rbx/rokit), Roblox Studio and Claude Code. Connecting them is in [docs/setup.md](docs/setup.md).

```powershell
git clone https://github.com/Jevoel16/rauto.git
cd rauto
rokit install
lune run build template
```

## Usage

In Claude, describe the game: "make a game where players run a floating noodle stall and upgrade it". Claude writes the brief, builds the game in `games/<name>/`, plays it and says what it couldn't test. To publish it, follow [docs/publishing.md](docs/publishing.md).

For an example, see [Don't Wake the Mushroom](games/spore-run/brief.md): run down one long path, take a mushroom from its keeper and carry it home. It grows in a pot, then walks out and earns coins. Every hour a hidden portal opens to a secret world, where one player has five minutes to pick rare mushrooms. They can take only what fits in their basket, and a boss hunts them, faster every second. To play it, run `lune run build spore-run` and open `build/spore-run.rbxl` in Studio.

<details>
<summary>Scripts</summary>

| Command                               | What it does                                                 |
| ------------------------------------- | ------------------------------------------------------------ |
| `lune run build <game>`               | Build `build/<game>.rbxl`; without a name, build every game  |
| `lune run save-map <game>`            | Copy `Workspace.Map` from the built place to the game's files |
| `lune run test`                       | Run all tests                                                |
| `stylua .`                            | Format                                                       |
| `selene lune tests template games`    | Lint                                                         |

</details>

<details>
<summary>Project structure</summary>

| Folder      | What's in it                                  |
| ----------- | --------------------------------------------- |
| `games/`    | One folder per game                           |
| `template/` | The starting point copied for each new game   |
| `lune/`     | Build, test and save-map scripts              |
| `tests/`    | Tests for those scripts                       |
| `docs/`     | Setup, publishing, decisions and the skill    |

</details>

<p align="right"><a href="#top">Back to top</a></p>

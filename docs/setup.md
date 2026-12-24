# Setup

## 1. Tools

Install [Rokit](https://github.com/rojo-rbx/rokit), then run this in the project folder. It installs the versions in `rokit.toml`.

```powershell
rokit install
```

## 2. Roblox Studio

1. Download Studio from [create.roblox.com](https://create.roblox.com) and sign in.
2. Open Assistant, then **…** > **Manage MCP Servers**.
3. Turn on **Enable Studio as MCP server**.

Any connected client can read and change every place you can open in Studio, not only the open one. Turn the switch off when you're not building.

## 3. Claude Code

`.mcp.json` tells Claude Code how to reach Studio. Open this folder in Claude Code, allow the `Roblox_Studio` server when it asks, and keep Studio open. Studio shows a green dot when it's connected.

If it doesn't connect, restart Studio, then Claude Code. Roblox's own guide: [Connect to the Roblox Studio MCP server](https://create.roblox.com/docs/studio/mcp).

## 4. The skill

The skill is a copy of [rauto-skill.md](rauto-skill.md). After changing that file, copy it again:

```powershell
Copy-Item docs\rauto-skill.md $HOME\.claude\skills\rauto\SKILL.md
```

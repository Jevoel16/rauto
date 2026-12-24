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

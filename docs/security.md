# Security

- **No accounts or secrets.** Rauto uses no API keys. Publishing happens by hand in Studio, so there is no key to leak.
- **Studio access.** While Studio's MCP switch is on, Claude can change any place the account can open. [Setup](setup.md) says when to turn it off.
- **Cheaters.** Game rules run on the server. The build skill requires checks on everything a client sends.
- **Free models.** Scripts inside Creator Store models are read before the model is kept.
- **Pinned tools.** `rokit.toml` pins each tool's version, and CI checks Rokit's checksum.

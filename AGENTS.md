# Instructions for coding agents (Claude, Codex, ...)

Read [docs/GUIDE.md](docs/GUIDE.md) first. It explains what this repo is for.

- **One module per folder** under `modules/<short-name>/`, starting from a copy of `modules/_template/`. Don't create code outside `modules/` except for docs and tooling.
- **Work on a branch** (`module/<short-name>`) and open a pull request. Never push to `main`.
- **Extracting from a game:** copy only the feature, not the game. Replace game-specific values (arena names, addresses, ship and map choices) with settings that have defaults. List every setting in the module README.
- **Every module needs** a filled-in `module.toml`, a README with a complete **Hook it in** section, and a row in the top-level README's table.
- **Never commit secrets:** no tokens, passwords, cookies, `.env` files, private hosts or IPs. If you find one, stop and tell the human.
- **Respect licences:** GPL-2.0 code (from dare-client or oss-client) stays GPL-2.0-compatible. Code from another project keeps its licence. Record the licence in `module.toml`.
- **Adopting a module into a game** happens in that game's repo, not here. Pin to a commit and record which one.
- If two games each have a version of the same feature, don't pick one silently. Write up the differences in the pull request and let the humans decide.

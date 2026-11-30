# How the SubSpace Foundation repos fit together

## The idea in one paragraph

Each of us builds our own game in our own repo, and nobody's game gets merged into anybody else's. When one of us makes a feature that would be good elsewhere, we **extract it into a module** here: one folder, with a short README that says what it does and how to hook it in. The other person, or their Claude session, then **adopts** just that module into their own game. The org's public repos are the shared base everybody builds on.

## The pieces

| Layer | Repo(s) | Who pushes | Visibility |
|---|---|---|---|
| **Base** | `dare-client` (client + browser port), `oss-core` (protocol, transport, formats) | Maintainers, through pull requests | Public. The GPL needs the client source public, because /play serves it |
| **Modules** | `foundation-modules` (this repo) | Any org member, through pull requests | Private while we shape it, public once it's ready |
| **Games** | One repo per game/zone, e.g. Chris's `dare-zone`, and one for each collaborator's game | Only that game's owner and their sessions | Owner's choice |

Games can live in this org or on their owner's own account. Either works; what matters is that each game is its own repo.

## Workflow 1: share a feature you built

1. In your game, find the feature's edges: its code, assets and config, and the points where your game calls it.
2. Copy `modules/_template/` to `modules/<short-name>/` on a new branch (`module/<short-name>`).
3. Move the feature's code in. **Strip out anything specific to your game**: hard-coded arena names, your server's addresses, your secrets, your ship and map choices. Make them settings with sensible defaults instead.
4. Fill in `module.toml` and the module README. The **Hook it in** section is the most important part. It lists, step by step, what a game has to call or register to use the module.
5. Add a row to the table in the top-level README.
6. Open a pull request. The other maintainer reviews it.
7. Optionally, switch your own game over to using the module copy, so there's only one version to fix.

## Workflow 2: adopt someone else's module

1. Read the module's README and `module.toml`. Check `works-with` against your stack (client fork, server, language).
2. Bring it into your game. Pick one way and note it in your game's docs:
   - **Copy (simplest):** copy the folder in, and record the module name and the commit you took it from.
   - **Dependency (Rust):** use a git dependency on this repo, pinned to a commit: `foo = { git = "https://github.com/subspace-foundation/foundation-modules", rev = "<commit>" }`.
3. Follow its **Hook it in** steps.
4. If you had to change the module to make it fit, send those changes back here as a pull request, so the next adopter gets them.

## Workflow 3: combine features from two games

Don't merge the games. Turn each feature you want into a module (workflow 1), then adopt it (workflow 2). If both games have their own version of the same feature, compare them in one pull request here, write up the differences in the PR description, and agree on one version.

## Rules

- **Nobody pushes straight to `main`.** Work on a branch, open a pull request, and the other maintainer approves it. (Inside your own game repo, use whatever rules you like.)
- **No secrets, ever.** No tokens, passwords, cookies, `.env` files or private server addresses. Use settings or environment variables, and document their names.
- **Commit identity:** commit under your chosen handle and an email that doesn't identify you (for example a `users.noreply.github.com` address, or a project address). Check yours with `git var GIT_AUTHOR_IDENT`.
- **Licences:** code derived from `dare-client` or oss-client is GPL-2.0 and must stay GPL-2.0-compatible. Code derived from `oss-core` is MIT. Code from any other project, such as a NullSpace-based client, keeps its original licence: check it before you extract anything. Every module states its licence in `module.toml`.
- **Credit the origin:** `module.toml` names which game a module came from and who wrote it.

## Finding modules from the wider community

Anyone can publish a module in their own repo. Add the GitHub topic **`subspace-foundation-module`** so it shows up in searches. Later, the site can list everything tagged with it, a bit like an add-on directory.

## Decisions still open

- The licence for this repo as a whole, needed before it goes public. Individual modules already state their own.
- When to make this repo public.
- A shared plugin interface (a stable set of hooks that modules plug into) once we've extracted a few modules and can see what they have in common.

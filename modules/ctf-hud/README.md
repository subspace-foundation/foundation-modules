# ctf-hud

The HUD for capture the flag, as a client pack (`foundation.ctf-hud`): each flag at home, taken
(and by whom) or dropped, the captures, the clock and the round, banners, an arrow toward a flag
that is away and off screen, and sounds for grabs, captures and the result. It draws one of three
layouts, and the zone, or an arena's owner, picks which.

| Layout | What it looks like |
|---|---|
| `classic` (default) | The score, clock and round in a panel at the top centre, a chip for each flag under it, banners in the middle. |
| `minimal` | A small score and clock in the top right corner and the flags' states under it; no panel, no objective. |
| `big-score` | The score four times as large at the top centre, the clock under it, for watching from far away or on a stream. |

## What it includes

- `pack/`: the pack (pack-format 0.4.0, API 2).
  - `manifest.toml`: the pack, its three `[[layout]]` entries (the first is the default) and
    `[files]`.
  - `scripts/main.lua`: decodes the zone's game-hud 0.2.0 messages, plays the sounds and draws.
    It reads the layout from `oss.settings()["feature.layout"]` at load and in `on_settings`.
  - `scripts/layouts.lua`: which layout to draw, and where each one puts things. It is pure (no
    `oss`), so the unit tests check it directly.
  - `assets/`, `sounds/`: the art, the display font and the sounds, unchanged from oss-client's
    `examples/ctf-hud` (GPL-2.0-or-later, Open SubSpace contributors).
- `feature/`: the pack-only feature bundle (feature-bundle 0.5.0): `feature.toml` with
  `[pack_settings.layout]` and `[owner] settings.layout`, plus the catalogue's README and
  changelog.
- `tests/`: `run.sh` runs every check with oss-pack, and `unit.lua` holds the unit tests, run in
  the client's own sandbox.

## Hook it in

1. Run a mode that marks its flags with game-hud 0.2.0 `object` markers and sends `HUD_STATE`,
   such as oss-server's `ctf` module.
2. Offer the pack: build the bundle (below), sign it, and install it in the zone or in an arena.
   A zone can also offer the pack zip (`oss-pack pack pack`) on its own, and then it draws
   `classic`.
3. Pick a layout: the zone keeps the choice as the bundle's `layout` setting and sends it to the
   pack as `feature.layout`. An arena's owner may pick any of the three for their arena.

Build and check:

```sh
OSS_PACK=/path/to/oss-pack modules/ctf-hud/tests/run.sh
cd /tmp && oss-pack pack /path/to/modules/ctf-hud/pack     # after editing the pack: refills [files]
oss-pack feature build modules/ctf-hud/feature --pack foundation.ctf-hud-1.1.0.zip
```

`feature build` writes the pack's SHA-256 into `feature.toml`; commit it with the pack.

## Settings

| Name | Default | What it controls |
|---|---|---|
| `feature.layout` | `classic` | The layout: `classic`, `minimal` or `big-score`. No setting, an unknown id, an older zone or a client without pack settings all draw `classic`. A change takes effect at once (`on_settings`). |

## Known limits

- **Owner check:** oss-pack does not check feature-bundle 0.5.0 pack choices yet
  (oss-client#320). Until it does, it refuses `[owner] settings.layout` as `owner_mismatch`, so
  `tests/run.sh` checks the bundle without `[owner]` and says it skipped that check. Set
  `STRICT=1` to make the skip a failure.
- **Layout check:** oss-pack does not check `[[layout]]` itself yet (oss-client#319). `run.sh`
  checks that the manifest's ids match `layouts.lua`.
- **No end-to-end test yet:** nothing yet runs each layout in a test zone. That waits on
  oss-server#219, the zone side of pack choices.
- **Two-team games:** the score shows your team and the best other team (or the top two).
- **Preview:** F9, F10 or F11 (the first one free) plays a preview in whichever layout is chosen.

# Upstream Sync

This fork follows three upstreams. `.github/upstream.json` records, for each, the last upstream commit someone reviewed
(ported or deliberately skipped). The weekly `upstream-watch` workflow lists everything newer in one open issue labelled
`upstream-watch` and closes it once nothing is new; `bash tool/upstream_watch.sh` prints the same report locally.

| Upstream | Reaches us through | How to take changes |
| --- | --- | --- |
| `concord-net/concord` `main` | `WENSHAO521/concord`, submodule `concord` | Merge the commit upstream FlClash pins into the fork's `main`, on top of our core patches, then move the pin, in the PR that ports that FlClash change. |
| `chen08209/prism_ui` `main` | `WENSHAO521/PSG_psa_ui`, submodule `plugins/prism_ui` | Bring the change into the mirror first, then move the pin. Never pin a commit that only exists upstream. |
| `concord-net/FlClash` `main` (was `chen08209/FlClash`) | nothing automatic | Read the diff and port by hand; see below. |

## FlClash since v0.9.6

Upstream v0.9.6 replaced the Go/mihomo core with its own Rust core, Concord, and we followed it. Upstream lands work
as a few very large commits that mix core, MITM, Tailscale and UI redesigns, so `git cherry-pick -x` rarely applies:

1. Take each new commit with `git cherry-pick --no-commit`, keep upstream's logic (`lib/core`, `lib/providers`,
   `lib/models`, `lib/manager`, `android/`, `services/helper`, `plugins/setup`) with our brand names, and keep our
   star-chart UI (`lib/views`, `lib/widgets`, `lib/ui`, `lib/pages`).
2. Upstream's new pages come in restyled to the star-chart look, not as upstream draws them.
3. Our own core customs live in the recipe patch (`recipePatchOf` in `lib/common/recipe.dart`): the fork's
   `health-check-interval` at 300 s for every testing group and provider, a TUN MTU of 1500 when the profile sets none,
   and geo URLs a profile pins winning over the app's. The memory limit is Concord's watchdog option.
4. Since v0.9.7 upstream calls the Rust plugin `plugins/native`. We still keep our own `tray`,
   `window`, `proxy` and `wifi_ssid` plugins and `launch_at_startup`, so upstream changes to those modules in
   `native` are not taken.

## Every sync

- Open the sync PR into `beta`, never `main`; stable follows after the beta is tested.
- Bump each `reviewed` in `.github/upstream.json` in the same PR, to the full commit id.
- Keep our migration steps first: when upstream adds an upgrade step, number it after ours.
- Merge with a merge commit so `tool/changelog.dart verify` keeps its hashes.

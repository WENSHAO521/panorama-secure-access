# Upstream Sync

This fork follows three upstreams. `.github/upstream.json` records, for each, the last upstream commit someone reviewed
(ported or deliberately skipped). The weekly `upstream-watch` workflow lists everything newer in one open issue labelled
`upstream-watch` and closes it once nothing is new; `bash tool/upstream_watch.sh` prints the same report locally.

| Upstream | Reaches us through | How to take changes |
| --- | --- | --- |
| `MetaCubeX/mihomo` `Alpha` | `WENSHAO521/mihomo` branch `FlClash`, submodule `core/Clash.Meta` | Merge `Alpha` into a branch of the fork, PR into `FlClash` (merge commit), then bump the submodule and run `go mod tidy` in `core/`. |
| `chen08209/prism_ui` `main` | `WENSHAO521/PSG_psa_ui`, submodule `plugins/prism_ui` | Bring the change into the mirror first, then move the pin. Never pin a commit that only exists upstream. |
| `concord-net/FlClash` `main` (was `chen08209/FlClash`) | nothing automatic | Read the diff and port by hand; see below. |

## FlClash since v0.9.6

Upstream v0.9.6 replaced the Go/mihomo core with its own Rust core, Concord, and lands work as a few very large commits
that mix Concord, MITM, Tailscale and UI redesigns. `git cherry-pick -x` no longer applies cleanly, and a squashed
`git diff | git apply` would pull Concord in. We stay on mihomo, so:

1. Read each new commit's message and the hunks under paths we share (`lib/`, `android/app`, `services/helper`).
2. Port only self-contained fixes as our own commits, naming the upstream commit in the body (`Upstream: <sha>`).
3. Skip anything that needs Concord, its IPC (`lib/core/api`, `concord/`), MITM, or upstream's dashboard and shell
   redesigns, which conflict with our star-chart UI.

## Every sync

- Open the sync PR into `beta`, never `main`; stable follows after the beta is tested.
- Bump each `reviewed` in `.github/upstream.json` in the same PR, to the full commit id.
- Keep our migration steps first: when upstream adds an upgrade step, number it after ours.
- Merge with a merge commit so `tool/changelog.dart verify` keeps its hashes.

# RSCode for Home Assistant

Home Assistant add-on that runs [RSCode](https://github.com/rokartur/rscode) —
VS Code rebuilt in Rust — inside Home Assistant, with the editor shown in your
browser via a built-in web desktop (noVNC).

## Install

1. Add this repository as an add-on store:
   **Settings → Add-ons → Add-on store → ⋮ → Repositories** →
   `https://github.com/<you>/<repo>` (the folder containing `repository.yaml`).
2. Install **RSCode Editor**, start it.
3. Open the RSCode panel (sidebar) — HA assigns the host port for the
   container's internal port 8080 automatically. The noVNC page shows the
   RSCode window. Click inside to give it keyboard focus.

## Pre-built images

The add-on uses pre-built images from `ghcr.io/noemis/harscode/rscode-<arch>` —
HA only downloads, no local build. The images are built and pushed by
`.github/workflows/build.yml` on every push to `main`. Make the package
public under the repo's **Actions → General → Workflow permissions**, or the
first workflow run will fail to publish to ghcr.io.

## Options

| Option | Default | Description |
| --- | --- | --- |
| `workspace` | `/config/rscode` | Folder opened in the editor (mapped from HA config). |
| `theme` | `dark` | GTK theme for the editor chrome. |
| `args` | — | Extra CLI args passed to rscode. |

## Notes

- The release `.deb` is downloaded once and cached in the add-on data dir, so
  restarts are fast. Delete the add-on data to force a re-download.
- Supports `amd64` and `aarch64`.
- The web desktop is unauthenticated by default; expose it on a trusted
  network or put it behind your reverse proxy with auth.
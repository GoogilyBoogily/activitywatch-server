# activitywatch-server

Headless [ActivityWatch](https://activitywatch.net) `aw-server-rust` + `aw-sync`
image, built for use as a **central read-only aggregator** on Unraid.

Each desktop/laptop runs ActivityWatch locally and uses `aw-sync` to write a
per-device sqlite file into a shared Syncthing folder. This container reads that
folder and presents one unified web UI, behind Caddy + Authentik.

## Image

```
ghcr.io/googilyboogily/activitywatch-server:latest
ghcr.io/googilyboogily/activitywatch-server:sha-<upstream-commit>
```

Built daily by GitHub Actions from upstream
[`ActivityWatch/aw-server-rust`](https://github.com/ActivityWatch/aw-server-rust)
`master`. The `:sha-<upstream>` tag lets you pin a known-good build if `master`
ever breaks.

The image bundles two binaries:

- `aw-server` — the server/UI/REST API on port `5600` (default command).
- `aw-sync` — the sync daemon.

The web UI (`aw-webui`, an upstream git submodule) is built with Node and
embedded into `aw-server` at compile time.

## Usage

**Server** (default command):

```
docker run -d --name activitywatch-server --network aw-net \
  -v /mnt/user/appdata/activitywatch/data:/root/.local/share/activitywatch \
  ghcr.io/googilyboogily/activitywatch-server:latest
# runs: aw-server --host 0.0.0.0
```

**Sync daemon** (reconciles peers' files in the Syncthing folder into the
server; `--sync-dir` is a global flag and must precede `daemon`, and the folder
must be writable):

```
docker run -d --name activitywatch-sync --network aw-net \
  -v /mnt/user/Sync/ActivityWatchSync:/sync \
  ghcr.io/googilyboogily/activitywatch-server:latest \
  aw-sync --host activitywatch-server --port 5600 --sync-dir /sync daemon
```

> The REST API has no authentication. Do not publish port `5600` to the host or
> internet — reach the UI only through an authenticating reverse proxy on an
> internal docker network.

Unraid Community-Apps templates for both containers live in
[`GoogilyBoogily/unraid-templates`](https://github.com/GoogilyBoogily/unraid-templates).

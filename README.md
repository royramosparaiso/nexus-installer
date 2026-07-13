# nexus-installer

One-liner installer + landing page for **Nexus OS**.

## Install

```bash
curl -fsSL https://nexus-os.dev/install.sh | bash
```

Requires Docker + Docker Compose v2. Runs the Console on `http://localhost:7000`.

While the custom domain is not live, use the Pages URL directly:

```bash
curl -fsSL https://royramosparaiso.github.io/nexus-installer/install.sh | bash
```

## What the installer does

1. Verifies Docker + Compose. On Linux it can install Docker via the official script (needs sudo).
2. Creates `~/.nexus-os/` and drops a `docker-compose.yml` pinned to `nexus-console:0.6.0`.
3. Pulls `ghcr.io/royramosparaiso/nexus-console` + `nexus-platform` + `postgres:17`.
4. Starts Console + Postgres, polls `/health`, opens the Console in the browser.

Rerun the same command any time to update to the latest tag.

## Configuration

Environment variables you can set before running the installer:

| Variable              | Default            | Meaning                                       |
| --------------------- | ------------------ | --------------------------------------------- |
| `NEXUS_VERSION`       | `0.6.0`            | Version tag to pull                           |
| `NEXUS_HOME`          | `$HOME/.nexus-os`  | Where compose file + volumes live             |
| `NEXUS_CONSOLE_PORT`  | `7000`             | Host port for the Console                     |

## Uninstall

```bash
curl -fsSL https://nexus-os.dev/uninstall.sh | bash
```

Stops the containers. Asks before deleting `$NEXUS_HOME`.

## Landing page

The landing under `docs/` is served by GitHub Pages. Push to `main` and the workflow deploys it. The install scripts are copied into the Pages artifact so `nexus-os.dev/install.sh` resolves.

To point the custom domain to Pages, drop `nexus-os.dev` into `docs/CNAME` once DNS is ready.

## Repos

| Repo                                                                             | Role                                     |
| -------------------------------------------------------------------------------- | ---------------------------------------- |
| [`nexus-core`](https://github.com/royramosparaiso/nexus-core)                    | Shared types, JWT protocol, HTTP client  |
| [`nexus-platform`](https://github.com/royramosparaiso/nexus-platform)            | Per-instance runtime (FastAPI + Postgres)|
| [`nexus-console`](https://github.com/royramosparaiso/nexus-console)              | Control plane (wizard + deployer)        |
| [`nexus-installer`](https://github.com/royramosparaiso/nexus-installer)          | This repo — installer + landing          |

## License

Apache 2.0 · © Ironbat Digital LLC

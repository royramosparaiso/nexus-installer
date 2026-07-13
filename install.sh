#!/usr/bin/env bash
#
# Nexus OS — one-liner installer
# Usage:
#   curl -fsSL https://nexus-os.dev/install.sh | bash
#
# What this does:
#   1. Verifies Docker + Docker Compose are installed (installs on Linux if not).
#   2. Creates ~/.nexus-os with a docker-compose.yml pinned to GHCR images.
#   3. Pulls postgres + nexus-console + nexus-platform images.
#   4. Starts Console + Postgres, waits for /health, opens the wizard in the browser.
#
# You can rerun this script safely — it upgrades to the latest tag in place.

set -euo pipefail

# ── config ─────────────────────────────────────────────────────────────────
NEXUS_VERSION="${NEXUS_VERSION:-0.6.0}"
NEXUS_HOME="${NEXUS_HOME:-$HOME/.nexus-os}"
CONSOLE_PORT="${NEXUS_CONSOLE_PORT:-7000}"
COMPOSE_URL="https://raw.githubusercontent.com/royramosparaiso/nexus-installer/main/docker-compose.yml"

# ── styling ────────────────────────────────────────────────────────────────
if [ -t 1 ]; then
    BOLD=$(printf '\033[1m')
    DIM=$(printf '\033[2m')
    RED=$(printf '\033[31m')
    GREEN=$(printf '\033[32m')
    YELLOW=$(printf '\033[33m')
    BLUE=$(printf '\033[34m')
    RESET=$(printf '\033[0m')
else
    BOLD=""; DIM=""; RED=""; GREEN=""; YELLOW=""; BLUE=""; RESET=""
fi

step() { printf "%s→%s %s\n" "$BLUE" "$RESET" "$1"; }
ok()   { printf "%s✓%s %s\n" "$GREEN" "$RESET" "$1"; }
warn() { printf "%s!%s %s\n" "$YELLOW" "$RESET" "$1"; }
die()  { printf "%s✗%s %s\n" "$RED" "$RESET" "$1" >&2; exit 1; }

banner() {
    cat <<'EOF'

  ███╗   ██╗███████╗██╗  ██╗██╗   ██╗███████╗    ██████╗ ███████╗
  ████╗  ██║██╔════╝╚██╗██╔╝██║   ██║██╔════╝   ██╔═══██╗██╔════╝
  ██╔██╗ ██║█████╗   ╚███╔╝ ██║   ██║███████╗   ██║   ██║███████╗
  ██║╚██╗██║██╔══╝   ██╔██╗ ██║   ██║╚════██║   ██║   ██║╚════██║
  ██║ ╚████║███████╗██╔╝ ██╗╚██████╔╝███████║██╗╚██████╔╝███████║
  ╚═╝  ╚═══╝╚══════╝╚═╝  ╚═╝ ╚═════╝ ╚══════╝╚═╝ ╚═════╝ ╚══════╝

EOF
    printf "  %sInstall your own personal AI operating system in one command.%s\n\n" "$DIM" "$RESET"
}

# ── platform detection ────────────────────────────────────────────────────
detect_os() {
    case "$(uname -s)" in
        Linux)  echo linux ;;
        Darwin) echo mac ;;
        MINGW*|MSYS*|CYGWIN*) echo windows ;;
        *) die "Unsupported OS: $(uname -s)" ;;
    esac
}

# ── docker install (Linux only) ────────────────────────────────────────────
install_docker_linux() {
    step "Installing Docker via the official script (needs sudo)…"
    if ! command -v curl >/dev/null; then die "curl is required"; fi
    curl -fsSL https://get.docker.com | sudo sh
    sudo systemctl enable --now docker
    if [ -n "${SUDO_USER:-}" ] || [ -n "${USER:-}" ]; then
        sudo usermod -aG docker "${SUDO_USER:-$USER}" || true
        warn "Added your user to the 'docker' group. Log out and back in for it to take effect (or run 'newgrp docker')."
    fi
}

ensure_docker() {
    if command -v docker >/dev/null 2>&1 && docker info >/dev/null 2>&1; then
        ok "Docker detected."
        return
    fi

    local os
    os=$(detect_os)
    case "$os" in
        linux)
            warn "Docker not found. Installing…"
            install_docker_linux
            ;;
        mac)
            die "Docker Desktop is required on macOS. Install it from https://www.docker.com/products/docker-desktop then rerun this script."
            ;;
        windows)
            die "Docker Desktop for Windows is required. Install it from https://www.docker.com/products/docker-desktop then rerun in a WSL2 shell."
            ;;
    esac
}

ensure_compose() {
    if docker compose version >/dev/null 2>&1; then
        ok "Docker Compose v2 detected."
        return
    fi
    die "Docker Compose v2 is required. Update Docker Desktop or install the compose plugin."
}

# ── main flow ──────────────────────────────────────────────────────────────
banner

step "Checking prerequisites…"
ensure_docker
ensure_compose

step "Preparing ${NEXUS_HOME}…"
mkdir -p "$NEXUS_HOME"
cd "$NEXUS_HOME"

step "Fetching docker-compose.yml (version ${NEXUS_VERSION})…"
curl -fsSL "$COMPOSE_URL" -o docker-compose.yml
ok "docker-compose.yml written to $NEXUS_HOME/docker-compose.yml"

# .env with the version pin and console port
cat > .env <<EOF
NEXUS_VERSION=${NEXUS_VERSION}
CONSOLE_PORT=${CONSOLE_PORT}
EOF

step "Pulling images…"
docker compose pull

step "Starting Console + Postgres…"
docker compose up -d

# ── wait for /health ───────────────────────────────────────────────────────
step "Waiting for Console to be ready on port ${CONSOLE_PORT}…"
attempts=0
until curl -fsS "http://localhost:${CONSOLE_PORT}/health" >/dev/null 2>&1; do
    attempts=$((attempts + 1))
    if [ "$attempts" -gt 60 ]; then
        warn "Console did not come up in 60 seconds. Check logs with: docker compose -f $NEXUS_HOME/docker-compose.yml logs console"
        exit 1
    fi
    sleep 1
done
ok "Console is up."

# ── open browser ───────────────────────────────────────────────────────────
url="http://localhost:${CONSOLE_PORT}"
case "$(detect_os)" in
    linux)   command -v xdg-open >/dev/null && xdg-open "$url" >/dev/null 2>&1 || true ;;
    mac)     open "$url" >/dev/null 2>&1 || true ;;
    windows) start "$url" >/dev/null 2>&1 || true ;;
esac

cat <<EOF

  ${BOLD}${GREEN}Nexus OS is running.${RESET}

  Console:      ${url}
  Data dir:     ${NEXUS_HOME}
  Version:      ${NEXUS_VERSION}

  Next steps:
    • Open the Console in your browser and complete the setup wizard.
    • To stop:    docker compose -f ${NEXUS_HOME}/docker-compose.yml down
    • To update:  curl -fsSL https://nexus-os.dev/install.sh | bash
    • To remove:  curl -fsSL https://nexus-os.dev/uninstall.sh | bash

EOF
